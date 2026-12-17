# Spec — Word Ark: Animal Rescue

## 1. Positioning (the one idea)
**"Group words. Free baby animals. Sail your Ark across four realms."**
A cozy word-rescue adventure. Every word group you complete helps a trapped baby animal; rescued
friends come aboard your Ark, become Companions with small helper perks, and fill your Rescue Log.
It is completely free: no ads, no purchases.

Category we own: **cozy word-rescue adventure** (not "relaxing associations", not "brain training",
not "merge bubbles"). Tone: warm, kind, playful, never guilt-tripping. Short sentences.

### Store identity (for metadata; in-game branding stays minimal)
- App Store name: **Word Ark: Animal Rescue** (23 chars) · iOS display name: **Word Ark**
- Subtitle (≤30): **Group Words, Free Baby Animals**
- Keywords (≤100, no name/subtitle repeats, no competitor names):
  `association,categories,connect,brain,vocabulary,cozy,relax,offline,sanctuary,daily,logic,sort,pets`
- Trademark search for "Word Ark" (USPTO / EUIPO / India) is JJ's task before submission → `TODO_FROM_JJ_TRADEMARK_CHECKED` flag in release gate.

## 2. What is preserved (must keep working exactly as before)
Phase 0 confirms each item from code and records it in `docs/locked.md`:
- Core loop: drag/merge word bubbles of the same category; merged bubbles stack words; a completed
  category turns into its category-name bubble and bursts; level goal "categories completed / total".
- Subcategory evolution (e.g., Giant + Immense + Enormous + Huge → "Big" continues merging).
- Special mechanics: Chain Lock, Animal Rescue (trapped animal with number), Mystery Capsule (realm-themed,
  releases hidden words), Frozen bubbles, Locked bubbles, Hidden "???" bubbles, Scrambled bubbles, and their combinations.
- Moves limit, stars (1–3), coins, the three boosters (current names in code: Link, Lightbulb, Compass — exact effects confirmed in Phase 0).
- 4 realms × territories (Phase 0 counts exactly; screenshots show 30 territories and 2,200+ levels), realm-specific bubble skins
  (pearl / lava rock / ice crystal / cloud) and realm backgrounds, 30 baby-animal mascots.
- Themes/backgrounds unlocked by level milestones, Daily Spin, treasure chests on the map, languages
  (English, Türkçe, Español, 日本語, Deutsch, Français + any others found), music/sound/haptics settings, lives/hearts with timer refill,
  "Practice Heart", tutorials for each mechanic, iPad layouts.
- Existing player progress (levels, stars, coins, boosters, unlocked themes, lives, settings) must survive the update via save migration.

## 3. What changes (high level)
| Old | New |
|---|---|
| Home = mascot + "Level N" + Gallery/Map | **The Ark** hub: deck scene with rescued friends, Companion, "Set Sail" CTA, Daily Rescue card, Fair Winds streak |
| Separate screens with back buttons | **Bottom tab bar** with 4 tabs: **Ark · Voyage · Daily · Journal** (+ Settings sheet from Ark) |
| Winding-path map with realm filter chips | **Voyage Chart**: realm carousel → territory "island" cards → level grid sheet with stars, difficulty and rescue icons |
| Gameplay HUD: moves box, progress bar, coins | New HUD: **Rescue Pod** (who you are saving), **Group Knots** (category progress), **Wind** (moves), **Toolbelt** dock for boosters |
| Popups (victory, failed, out of moves) | **Rescue Card** results screen, **"So close"** sheet, **Out of Moves** sheet with coins-only options |
| Gallery (themes) | **Backdrops** inside the Ark → Customize |
| Shop "Cosmic Supply" | **Ark Supplies** (coins only, earned by play) |
| Loading screen with "MERGE BUBBLES — OCEAN KINGDOM" logo | **"Setting sail…"** tide loader, no name |
| Splash "cohere" | Small "Word Ark" wordmark |
| No meta beyond levels | Ark Roster, Companions & perks, Rescue Log, Voyage Rank, Achievements, Daily Rescue + streak, Weekly Realm Festival, Word Journal |
| No juice systems | Ripple Combo, realm Special Bubbles, Treasure Tide, Fair Winds win streak, Name-It bonus |
| Flat difficulty | Difficulty tiers (Easy / Medium / Hard 🔥 / Super Hard 💀) with clear map markers and fair move budgets |
| — | Accessibility: Easy-Read font, text size, colorblind patterns, reduce motion; Local notifications (opt-in) |

## 4. Information architecture & navigation
- **Root**: `ArkShell` scene with a persistent bottom **TabBar** (Ark, Voyage, Daily, Journal), top **ResourceBar**
  (Hearts with refill timer, Coins), and a content area that swaps tab screens with a horizontal tide slide.
- **Settings**: gear button on the Ark tab only → full-height bottom sheet.
- **Gameplay** is a full-screen scene pushed over the shell (tab bar hidden); exiting returns to the tab that launched it.
- **Back behavior**: every pushed screen/sheet has a visible close/back control (top-left back chevron or sheet grabber + ✕);
  swipe-down dismisses sheets. No dead ends.
- Deep entry points: Ark "Set Sail" → next unplayed level; Voyage level cell → Level Preview sheet → Play; Daily tab → Daily Rescue level; Journal → card detail.

## 5. Screens (layout + content)
### 5.1 Splash (≤1.2 s after engine ready)
Realm-gradient background (Ocean colors), small centered "Word Ark" wordmark (≤ 40% width), soft bubble rise. No other text.

### 5.2 Loader ("Setting sail…")
Animated tide line rising at the bottom, the Ark silhouette bobbing, rotating hint line from a list of 12 tips (see Copy Deck). Never shows a name/logo.

### 5.3 First-launch onboarding (playable, ≤ 90 s, skippable after beat 1)
- **Beat 1 — "A storm scattered the little ones."** 3-second illustrated moment: waves, bubbles drifting, a baby octopus inside one bubble (existing octopus art).
- **Beat 2 — Playable tutorial (existing Level 1 content)** with a hand guide; the baby octopus is shown in the Rescue Pod. Copy: "Drag words that belong together." → "Lion, Tiger, Cat… all big cats!" → "Complete the group to free a friend."
- **Beat 3 — First rescue**: bubble cracks, octopus hops to the Ark icon. Rescue Card: "Pip the baby octopus is safe!"
- **Beat 4 — Welcome aboard**: the Ark tab opens with Pip on deck as active Companion, Daily Rescue card visible ("Unlocks after Level 5 — 4 to go"), streak card at 1. One coach mark: "Tap Set Sail to continue your voyage."
- Returning players (migrated save with progress > Level 1) skip onboarding and see a one-time **"Your voyage continues"** sheet explaining the Ark in 3 bullets, with all friends they already earned already aboard (derived from progress).

### 5.4 Ark tab (home hub)
- Top: ResourceBar. Right: gear (Settings).
- Center: **Ark deck** (illustration built from existing realm art + simple deck layer) with up to 8 rescued friends placed on deck slots, gently idling. Tap a friend → Friend sheet (name, realm, perk, "Make Companion").
- **Companion badge** (left): portrait + perk line.
- **Set Sail** primary button: "Set Sail · Level {n}" with the territory name under it.
- Two cards: **Daily Rescue** (status/streak) and **Fair Winds** (win streak, next reward).
- Secondary row: **Roster** (all friends), **Customize** (Backdrops), **Supplies** (coin shop), **Daily Wheel**.

### 5.5 Voyage tab (level selection)
- **Realm carousel** (4 large cards: Ocean, Fire, Ice, Heaven) with realm art, stars collected / total, friends rescued / total. Locked realm shows "Reach Level {x}" with lock.
- Selecting a realm shows its **Territory list** as horizontally snapping island cards (existing territory art, mascot portrait, level range, stars, completion ring).
- Tapping a territory opens the **Level Grid sheet**: 5-column grid (6 on iPad), each cell = level number, stars, difficulty marker (🔥 Hard, 💀 Super Hard), rescue icon if the level contains an Animal Rescue, treasure icon where a chest exists. Current level cell pulses. Locked cells dimmed.
- **Level Preview sheet**: territory, difficulty, groups, moves, special mechanics icons with one-line explanations, best stars, Fair Winds boosters that will be pre-equipped, "Play".
- "Jump to current" floating chip.

### 5.6 Gameplay screen
- **Top-left**: Pause (circular). **Top-center**: **Group Knots** — a rope with one knot per category; knots tie (fill) as groups complete; level number small above. **Top-right**: **Wind** moves counter (sail icon + number; pulses amber at ≤5, red at ≤3).
- **Under top bar**: **Rescue Pod** chip — portrait of the trapped animal + "Free {name} · {k} left" (Animal Rescue levels) or the territory friend + "Next friend in {n} levels" (other levels). Combo meter appears to its right when active.
- **Board**: existing bubble board and mechanics, unchanged rules; restyled feedback only (see Motion spec).
- **Bottom**: **Toolbelt** — a curved dock with three booster slots (new display names decided in Phase 0 from their real function, e.g. "Kin Thread", "Lantern", "Compass") with counts; tapping a slot with count 0 opens Ark Supplies sheet (coins). Special Bubble tray slot appears in the dock when one is earned.
- **Results**: Rescue Card (full screen card): stars pop, coins (base + Treasure Tide + Name-It + streak), rescued friend moment if any, Fair Winds progress, buttons "Next Level" (primary) and "Voyage" (secondary).
- **Out of moves sheet**: "So close! {g} group(s) left." Options: "+5 moves · {price} coins" (escalates once), "Second Wind · free" (once per day), "Try again" (uses 1 heart), "Leave".
- **Level failed sheet**: "The tide turned." Retry (1 heart) / Voyage.

### 5.7 Daily tab
Daily Rescue card (today's puzzle, reward, streak flame with day count, Streak Shields), 7-day streak track, Weekly Realm Festival card (this week's realm, 10 festival levels progress, badge), Daily Wheel shortcut.

### 5.8 Journal tab
Segments: **Words** (Word Cards collected; search; card detail with category, member words and meaning lines), **Rescue Log** (all rescued friends, counts per realm), **Achievements** (list with progress), **Stats** (levels, stars, groups completed, best combo, longest streak, words learned).

### 5.9 Settings sheet
Sound, Music, Haptics · Language · Easy-Read Font · Text Size (100/115/130%) · Colorblind Patterns · Reduce Motion (System/On/Off) · Notifications (Daily reminder time, Hearts full) · Privacy Policy · Terms of Use · Support · Copy Player ID (`WA-xxxxx`) · About (version, credits, licenses).

## 6. Systems (rules & numbers — all tunables in `res://ark/config/economy.tres` or `.json`)
### 6.1 Economy (coins only, earned by play; no purchases)
| Source / Sink | Value |
|---|---|
| Level win | 30 + 10 × stars (Hard ×1.5, Super Hard ×2, rounded) |
| Treasure Tide | 5 coins per leftover move, max 60 per level |
| Name-It bonus | +15 coins per correct pick |
| Daily Rescue win | 100 + 10 × streak day (bonus cap +70) |
| Festival level win | normal reward ×1.5 |
| Map treasure chests | keep existing amounts |
| Booster (each) in Ark Supplies | 250 |
| +5 moves (out of moves) | 300, then 450 on the second buy in the same attempt; max 2 buys per attempt |
| Second Wind (+5 moves) | free, once per local calendar day |
| Hearts | keep existing max and regen interval (Phase 0); refill all = 300 coins; Practice Heart stays free |
| New installs | 1,500 coins + 2 of each booster |
| Migrated players | keep existing balances; add one-time welcome gift: +1 of each booster |

### 6.2 Ripple Combo
Correct merges within **2.5 s** of the previous correct merge raise combo x2 → x3 → x4 (cap). Combo ends on timeout or a rejected/invalid merge attempt. Rewards: +2 coins per merge at x2, +3 at x3, +4 at x4 (added at level end). Feedback: combo chip, rising pitch, haptic step.

### 6.3 Special Bubbles (realm-specific)
Completing **2 categories in a row without a rejected/invalid merge attempt** spawns one Special Bubble in the Toolbelt tray (max 1 held; consumed in this level only; not saved).
- Ocean — **Pearl Pulse**: auto-merges one correct word into its best partial group.
- Fire — **Ember Burst**: breaks one Frozen or Locked bubble (if none, acts as Pearl Pulse).
- Ice — **Frost Hold**: +3 moves.
- Heaven — **Sky Breeze**: reveals all Hidden "???" and unscrambles Scrambled bubbles on board (if none, +2 moves).
Effects must use the existing mechanic APIs (no rule rewrites).

### 6.4 Treasure Tide
On win, each leftover move becomes a small bubble that floats up and pops into coins (5 each, cap 60). Tap anywhere to fast-forward. Reduce Motion: show total instantly.

### 6.5 Fair Winds (win streak)
Consecutive first-attempt wins: 3 → 1 random booster pre-equipped for the next level, 5 → 2, 7+ → 3 (one of each). Losing an attempt or quitting a level resets to 0. Pre-equipped boosters are free and only for that level (shown in Level Preview and Toolbelt with a wind badge).

### 6.6 Difficulty tiers & move budgets
- Tier by level index for levels ≥ 16 using the 10-level cycle position p = ((level-1) mod 10)+1: p 1–3 Easy, 4–6 Medium, 7 Hard, 8 Easy, 9 Medium, 10 Super Hard. Levels 1–15: Easy/Medium except Level 12 = Hard.
- `min_moves` per level computed by the solver in `res://tools/level_solver.gd` from the confirmed merge rule (Phase 0) and mechanics.
- New moves = `min_moves + buffer` (Easy +8, Medium +4, Hard +2, Super Hard +1), clamped to `[min_moves + 1, original_moves + 6]`. Original moves kept in a backup field; migration is data-only and reversible.
- Hard/Super Hard give the reward multipliers above and show 🔥/💀 everywhere the level is referenced.
- Every level must be solvable within its moves (solver check in content lint).

### 6.7 Name-It bonus
When a category completes, a small 3-choice chip row appears for 3 s (non-blocking): the real category name + 2 decoys from other categories of the same realm. Correct tap = +15 coins and sparkle; wrong/ignored = no penalty. Off in tutorial levels 1–5. Setting: "Name-It Bonus" toggle (default on). The board stays interactive; the row never blocks bubbles.

### 6.8 The Ark: Roster, Companions, Rescue Log, Voyage Rank
- **Roster**: 30 friends (existing mascots, one per territory). A friend joins when the player completes the **first level of its territory** (onboarding gives Pip, the baby octopus of the first Ocean territory).
- **Companion**: exactly one active. Perks (one per friend, deterministic table in `res://ark/data/friends.json`), types:
  +1 move at level start · first Lantern use free per level · reveal 1 Hidden bubble at start · crack 1 Frozen at start · +10% level coins · +1 Treasure Tide cap (+10 coins). Values small; never trivializes Hard levels.
- **Rescue Log**: counts baby animals freed in Animal Rescue levels + friends joined.
- **Voyage Rank** from total stars: Deckhand (0) · Sailor (60) · Navigator (250) · First Mate (700) · Captain (1,500) · Admiral (3,000) · Ark Keeper (5,000). Shown on the Ark.
- **Backdrops**: existing themes and unlock milestones, presented under Ark → Customize; applying a backdrop works as before.
- **Daily Wheel**: existing Daily Spin restyled; free once per local day; rewards and their probabilities listed on the wheel screen.
- **Achievements** (local, ≥ 25): realm completions, rescues (1/10/50/100), streaks (3/7/30), combos (x4), Name-It (10/100), words learned (50/250/1000), festivals completed.

### 6.9 Daily Rescue
- Unlocks after Level 5. One puzzle per local calendar day, selected deterministically from a pool of Medium-tier levels using seed = `YYYYMMDD` (same day → same puzzle). Plays with Daily background tint and a featured friend.
- Streak +1 per day completed; missing a day consumes a **Streak Shield** if available (earn 1 every 7-day streak, hold max 2), else streak resets.
- Clock guard: if device date is earlier than the last completed date, no reward is granted and the streak is not changed.
- Does not consume hearts.

### 6.10 Weekly Realm Festival
- Realm = `ISO week number mod 4` → Ocean, Fire, Ice, Heaven. 10 festival levels picked deterministically (seed = ISO year*100 + week) from that realm's Easy/Medium pool. Reward ×1.5 coins, a Festival badge in Journal on completing all 10. Resets each ISO week. Offline and deterministic.

### 6.11 Word Journal
- Every completed category becomes a Word Card (category name + member words + realm).
- Meaning lines: `res://ark/data/word_cards.json` covers every category in Levels 1–300 and the Daily/Festival pools: one plain-English line about the category (≤ 14 words) and, for the least common word in that category, one meaning line (≤ 12 words). Each entry has `"review_status": "needs_jj_review"` until JJ confirms. Cards outside this scope show category + words only (complete design, not a placeholder).
- "Words learned" stat = unique words in collected cards.

### 6.12 Local notifications (opt-in, iOS only)
- Never ask at launch. Soft pre-prompt sheet after Level 10 is completed OR after the first Daily Rescue (whichever comes first): "Want a gentle nudge when a new friend needs rescuing?" [Yes, remind me] [Not now]. Only "Yes" triggers the iOS permission prompt.
- Types: Daily Rescue reminder at a user-chosen time (default 19:00 local), Hearts full (only if hearts were empty). Max 1 notification per day total. No promotional content.
- Settings toggles; if permission denied, the row explains and offers "Open iOS Settings".
- Implemented via a small native iOS plugin (see Phase 11) with a GDScript wrapper that safely reports "not available" on non-iOS platforms.

### 6.13 Accessibility
Easy-Read font (Atkinson Hyperlegible, SIL OFL; Japanese and other scripts fall back to the existing font), text size 100/115/130%, colorblind patterns (merged groups and states get a pattern/shape badge, not color only), Reduce Motion (System/On/Off; System reads iOS setting via the plugin), haptics toggle, all touch targets ≥ 44 pt.

## 7. Motion language (see docs/rules/motion.md for implementation)
- Global: soft, buoyant, responsive. Press feedback < 100 ms. No blocking animation longer than 1.2 s; long sequences are tap-to-skip.
- Realm personalities: **Ocean** buoyant (sine bobs, wobbly bubbles, ripple rings) · **Fire** snappy (fast scale-in, ember sparks, short glow flicker) · **Ice** crisp (tiny overshoot, crystalline shatter, frost fade) · **Heaven** floaty (slow drift, halo glow, feather particles).
- Reduce Motion: replace movement/scale with 120 ms fades; no particles, no shakes, no parallax.

## 8. Copy Deck (rewrite all player-facing text with these; localize to every existing locale)
- Tagline: "Group words. Free baby animals. Sail your Ark."
- Splash: (wordmark only)
- Loader tips (rotate): "Words that belong together set a friend free." · "Stuck? Light the Lantern to see where a word belongs." · "Two groups in a row? A Special Bubble washes ashore." · "Leftover moves turn into Treasure Tide coins." · "Win three in a row to catch the Fair Winds." · "Every friend aboard lends a helping perk." · "Frozen bubbles crack when you merge nearby." · "Chained bubbles open after other groups are done." · "A Mystery Capsule hides words until you complete a group." · "Scrambled letters settle once you start their group." · "A new Daily Rescue waits every day." · "Visit the Journal to see every word you've learned."
- Onboarding: "A storm scattered the little ones." · "Drag words that belong together." · "Complete the group to free a friend." · "Pip the baby octopus is safe!" · "Welcome aboard. Every word group helps another friend home." · "Tap Set Sail to continue your voyage."
- Returning players sheet: title "Your voyage continues" · bullets "Your friends are already aboard the Ark." · "Pick a Companion for a helping perk." · "A Daily Rescue and Weekly Festival are waiting."
- Tabs: Ark · Voyage · Daily · Journal
- Ark: "Set Sail" · "Companion" · "Fair Winds" · "Roster" · "Customize" · "Supplies" · "Daily Wheel"
- Voyage: "Voyage Chart" · "Jump to current" · "Reach Level {x} to unlock" · difficulty labels "Easy" "Medium" "Hard" "Super Hard"
- Level Preview: "{n} groups · {m} moves" · "Play"
- HUD: "Free {name} · {k} left" · "Next friend in {n} levels" · "Combo x{n}"
- Results: "Rescued!" (rescue levels) / "Voyage on!" (others) · "Next Level" · "Voyage"
- Out of moves: "So close! {g} group left." / "{g} groups left." · "+5 moves" · "Second Wind · free today" · "Try again" · "Leave"
- Failed: "The tide turned." · "Try again" · "Voyage"
- Empty states: Journal Words "Complete a group to collect your first Word Card." (shown with 3 sample cards from the tutorial already collected after onboarding, so it is never empty in practice) · Achievements always listed with progress.
- Notifications: "A new Daily Rescue is waiting — {friend} needs you!" · "Your hearts are full. Ready to sail?"
- Mechanic tutorials (rewrite in this tone, keep their triggers): Chain Lock "Chained bubbles open after other groups are done." · Animal Rescue "Complete full groups to break the bubble and free the baby animal." · Mystery Capsule "Complete groups to open the capsule and release hidden words." · Frozen "Frozen bubbles can't move. Merge nearby to crack the ice." · Locked "Locked bubbles open as groups are completed." · Hidden "'???' bubbles reveal their word as you progress." · Scrambled "Scrambled letters settle once you start their group." · Subcategory "Some groups become a new word — keep merging!"

## 9. Compliance summary (details in docs/rules/appstore-compliance.md)
No ads, no tracking, no IAP → no ATT prompt; privacy label "Data Not Collected" unless Phase 0 finds analytics (then decided in D-ANALYTICS). Privacy Policy, Terms, Support URLs required (TODO_FROM_JJ). Age rating 4+. No "For Kids" wording. Notifications opt-in, non-promotional. Unique name/icon/screenshots; review notes explain originality.

## 10. Non-goals (this version)
Ads, IAP, subscriptions, accounts/login, cloud save, Game Center, widgets, Android build, multiplayer, server-driven content, new realms or new art packs beyond UI chrome.
