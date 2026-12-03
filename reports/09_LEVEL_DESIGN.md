# 09 — Level Design & Progression

## 1. Authoring Architecture

Levels live in `res://data/levels/levels.json` (loaded and cached by `LevelRepository`, validated by `LevelSchema`, and mathematically verified by `LevelSolver`). All category names, word sets, subcategories, wave schedules, and move counts are original English content authored for Cohere.

### Schema (`LevelSchema.normalize_level`)
- `id`, `name`, `moves`, `goal`
- `streak_required` (default `5`), `streak_bonus` (default `1`), `spend_move_on_invalid` (default `true`), `coin_reward` (default `50`)
- `tutorial_id`, `mechanic_intro`, `lesson`
- `sets[]`: `{ id, title, words[], required_size, spawn_word, spawn_set, is_subcategory, wave }`
- `waves[]`: `{ index, trigger_pops, words[] }` (derived automatically when omitted so subcategory result tokens never prematurely spawn in initial waves)
- `modifiers{}`: per-word modifier map supporting `frozen` (`frozen_layers`), `locked`, `hidden`, and `scrambled`

## 2. Campaign Scope & Observed Statistics (`levels.json`)

- **Total playable levels:** `35` (`L01` through `L35`)
- **Move budgets:** `35` to `56` moves
- **Category clear goals:** `6` to `15` per level
- **Subcategory sets:** `33` nested subcategories across the campaign
- **Modifier placements:** `25` frozen bubbles, `19` locked bubbles, `16` hidden `?` bubbles, `14` scrambled bubbles

## 3. Onboarding & Pacing Curve

| Level | Title | Moves | Goal | Progression / Mechanic Milestone |
|---|---|---|---|---|
| **L01** | First Orbits | 50 | 6 | `first_merge` interactive tutorial (drag guide hand + prompt banner) |
| **L02** | Double Wave | 35 | 9 | Introduces multi-wave top drops; unlocks **Link** booster (`x1`) on clear |
| **L03** | Nested Meanings | 38 | 10 | First **Subcategories** mechanic (`subcategories` modal + in-place transform) |
| **L04** | Crossroads | 36 | 10 | Dual subcategories feeding parent themes; unlocks **Lightbulb** booster (`x1`) on clear |
| **L05** | Rising Tide | 38 | 10 | First level with Lightbulb booster unlocked |
| **L07** | Compass Rose | 42 | 12 | Unlocks **Compass** booster (`x1`) on clear *(Note: L08 introduces Compass in HUD)* |
| **L08** | True North | 42 | 12 | `compass_booster` milestone |
| **L10** | Cloud Threshold | 44 | 13 | Unlocks `Cloudy Blue` theme (`10` completed levels) |
| **L11** | Frosty Orbit | 40 | 10 | Introduces **Frozen** bubbles (`frozen_bubbles` modal) |
| **L14** | Vaulted Stars | 42 | 11 | Introduces **Locked** bubbles (`locked_bubbles` modal) |
| **L17** | Nebula Veil | 42 | 12 | Introduces **Hidden (`?`)** bubbles (`hidden_bubbles` modal) |
| **L19** | Anagrams in Space | 42 | 12 | Introduces **Scrambled** bubbles (`scrambled_bubbles` modal) |
| **L20** | Golden Coastline | 46 | 13 | Unlocks `Golden Coast` theme (`20` completed levels) |
| **L35** | Grand Cosmic Finale | 56 | 15 | All 4 modifiers combined with multi-branch subcategories; unlocks `Violet Sky` theme |

## 4. Solver Validation (`test_solver.gd`)

Every single level (`L01`–`L35`) is proven solvable without deadlocks, unreachable held words, or insufficient move budgets by `LevelSolver.solve_level()`:
- Minimum optimal merges range from **18 merges** (`L01`, slack = 35 moves including streak bonus) up to **43 merges** (`L34`, slack = 19 moves) and **42 merges** (`L35`, slack = 22 moves).
- `SOLVER_SUMMARY total=35 failed=0`.
