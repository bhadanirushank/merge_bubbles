# 04 — Gameplay Specification

## 1. Core Loop (Directly Observed — Android APK 1010.0.0)

1. **Level Start:** Initial bubble wave(s) spawn above the visible board and fall under gravity into an organic, non-grid heap resting along the bottom dock boundary.
2. **Selection & Dragging:**
   - Player presses and **drags** any interactable bubble (topmost hit under pointer if overlapping).
   - While dragging, the dragged bubble lifts to the foreground (`z_index` raised), scales up slightly (`1.06×`), shows a subtle white selection rim, and softens collision pushing against neighbors (or smoothly glides over them) while trailing pointer position.
   - Single-tapping a bubble without dragging gives a gentle tactile bounce/jiggle and **does not** trigger a merge (`05a_tap1.png` / `05b_tap2.png`).
3. **Merge Evaluation (on Release over Target Bubble):**
   - **Self-drop or empty-space release:** Bubble settles back into physics simulation with **0 move cost** and **no streak reset**.
   - **Invalid Merge** (target is a different `category_id`, or either bubble is locked/frozen/transforming):
     - Consumes **1 move** (`moves -= 1`).
     - Resets consecutive merge streak to **0** (`streak = 0`).
     - Plays **crimson-red error flash** + horizontal shake (~700ms) + gentle separation impulse between both bubbles.
     - Checks `moves <= 0` failure condition.
   - **Valid Merge** (same `category_id`, both interactable):
     - Consumes **1 move** (`moves -= 1`).
     - Increments consecutive streak (`streak += 1`). If `streak >= streak_required` (`5`), grants `+1` bonus move (with fly-out badge animation) and resets `streak = 0`.
     - Dragged bubble's words combine into the target bubble (`target.words += dragged.words`), dragged bubble shrinks/merges into target, target plays squash-and-stretch punch.
     - **Visual stack state:**
       - `2` words (of 4, or `< group_size - 1`): clear/pale glass with **lavender-magenta rim glow** (`07_l2_mid1.png`).
       - `group_size - 1` words (e.g., `3` of `4`, or `2` of `3`): **emerald-green translucent glass** (`07_l2_mid1.png`, `10_l2_colors_pop.png`).
4. **Category Completion (`words.size() == required_group_size`):**
   - **Normal Category:**
     - Stack transforms into a large **cyan-azure category bubble** showing `category.title` with star-sparkles (~600ms transform, ~1200ms hover).
     - **Automatically pops** (no tap needed): emits burst particles + rising tiny glass bubble fountain (`_fountain`), increments `countable_pops` and `displayed_pops` (`cleared += 1`), flashes the top-center `Level N / X/Y` pill, and releases any pending wave triggered at `cleared`.
   - **Subcategory (`is_subcategory == true`):**
     - Stack transforms briefly into large cyan-azure bubble displaying `spawn_word` (~800ms).
     - Increments `cleared += 1` (`24a -> 24b`) and triggers any pending wave.
     - Instead of vanishing, **shrinks in place** into a normal-sized clear glass playable word bubble (`spawn_word`, belonging to `spawn_set`).
5. **Win & Failure Rules:**
   - **Victory (`IsComplete`):** Triggered once `cleared >= goal` (even if `moves == 0` on the final merge that completed the final category!). Transitions through board clear + bubble fountain into `PERFECT!` (`WinPopupView`), awarding `50` coins (configurable) and advancing `Next Theme` (`+1/10`) and `Next Reward` milestones (`Link` unlock after Level 2, `Lightbulb` after Level 4, `Compass` after Level 7).
   - **Out of Moves / Failure (`IsFailed`):** Triggered when `moves <= 0`, no category auto-pop is in progress that reaches `goal`, and no valid auto-completion finishes the level. Opens `Out of Moves!` (`RevivePopupView`: `+5 moves Free` or `+15 moves` for `1500` coins). Closing `X` opens `Are you sure?` (`You will lose 1 Life!`), which deducts `1` heart (starting the `30:00` refill timer if below `5`) and opens `Level failed!` (`Retry` restarts level if hearts > 0, or `Lives` / `OutOfHearts` if 0).

## 2. Boosters Specification

| Dock Slot (L->R) | Booster | Evidence Status | Behavior |
|---|---|---|---|
| 1 | **Settings Gear** | Directly Observed | Opens `InGameSettingsPopupView` (Music, Sound, Haptics, Themes, Quit Level) |
| 2 | **Link** | Directly Observed (Level 3) | Unlocks after Level 2 (`1` free charge). Picks an active category on board, highlights its bubbles with golden rings, swoops & merges them into completion for **0 moves**. When 0 charges, shows `1200` coin price |
| 3 | **Lightbulb** | Static + Original Design | Unlocks after Level 4 (`1` free charge). Highlights one valid matching pair/stack with pulsing cyan-gold halos + draws a soft shimmer tether for 3.5s so player spots a guaranteed match (0 moves; consumes charge only if a match exists) |
| 4 | **Compass** | Static + Original Design | Unlocks after Level 7 (`1` free charge). Automatically finds and pulls together one valid matching pair (merging 2 matching bubbles into 1 stack for **0 moves**) |

## 3. Special Bubble Modifiers (Modular Extension Points — Marked Original Design)

Because `U-008` (method bodies for `Frozen`, `Locked`, `Chain`, `Hidden`, `Scrambled`, `Syllable`, `Chameleon`, `Surprise`) was unverified in Levels 1–3, these are implemented cleanly as **data-driven original designs** introduced gradually in Levels 11–35 (with explicit Mechanic Introduction cards and documented as `Original Design`):
- **Frozen (`frozen: int`):** Encased in frost; thaws by 1 stage each time an adjacent/board category pops (or any `2` valid merges occur). Cannot be dragged or merged while frozen > 0.
- **Locked (`locked: bool`, `key_id`):** Padlock band; unlocks when any category pops (or matching key word merges).
- **Hidden (`hidden: bool`):** Shows `"???"` until an adjacent bubble merges or pops, revealing its word.
- **Scrambled (`scrambled: bool`):** Letters appear lightly shuffled until tapped once to unscramble (or hovered), teaching careful reading.
