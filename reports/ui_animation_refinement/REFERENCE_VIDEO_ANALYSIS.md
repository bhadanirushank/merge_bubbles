# Reference Video Analysis (`Screenrecorder-2026-12-03-17-40-41-614.mp4`)

## 1. Stream & Technical Metadata (`ffprobe`)

- **File:** `C:\Users\rushank\Desktop\Screenrecorder-2026-12-03-17-40-41-614.mp4`
- **Resolution:** `1220 × 2712` (`9:20` portrait)
- **Codec:** HEVC (`hvc1`, `yuv420p`, `bt709`)
- **Duration:** `71.963 s` video / `72.028 s` container (`6,349` frames, avg frame rate `~88.226 fps`, `~11.33 ms/frame`)
- **Audio:** `44.1 kHz` AAC mono (`264.6 kbps`, `3,100` frames)
- **Extracted Artifacts:**
  - `reports/reference_video_analysis/overview_1fps/sec_001.png` .. `sec_072.png`
  - `reports/reference_video_analysis/sheets/overview_2fps_01.jpg` .. `04.jpg`
  - `reports/reference_video_analysis/sequences/sheet_home_to_subcat.jpg`, `sheet_merge_13_19.jpg`, `sheet_merge_22_32.jpg`, `sheet_fail_54_68.jpg`, `sheet_butter_flour_60fps_01.jpg` & `02.jpg`, plus native `1220×2712` keyframes (`key_*.png`).

## 2. Complete Timeline Breakdown (`0.0 s` – `72.0 s`)

| Timestamp | Surface / State | Directly Observed Behavior |
|---|---|---|
| `0.0s – 4.3s` | **Home Hub (`key_home_1220.png`)** | Profile avatar (`Lvl 21` lock pill), Hearts pill (`4`, `29:32 -> 29:29` ticking every second + green `+`), Coins pill (`400` + `+`), Gear circle; centered bobbing cosmic character atop iridescent sphere with small orbiting bubbles; bottom `Gallery` \| framed green `Level 3` \| `Lvl 21` Trophy pedestal. |
| `4.3s – 5.2s` | **Transition Fade** | Clicking `Level 3` triggers a smooth ~450ms fade-to-black curtain, revealing the dark backdrop and `Subcategories` showcase (`sheet_home_to_subcat.jpg`). |
| `5.2s – 9.2s` | **Subcategories Showcase (`key_subcat_1220.png`)** | Full-screen dark dim overlay showing `"Subcategories"`, `"New item unlocked!"`, glowing cyan orb `"Giant / Immense / Enormous / Huge"`, curved white arrow pointing down-right into clear glass `"Big"`, violet pill banner (`"Some categories turn into new words. Keep merging to discover new matches!"`), staggered fade-in `"Tap to continue"`. |
| `9.2s – 11.5s` | **Wave Entry (`key_board_1220.png`)** | 20 glass bubbles settle naturally into staggered columns across the lower 60% of the board (`Mascara`, `Garbage`, `Skincare`, `Gym Socks`, `Flour`, `Butter`, `Ghost Story`, `Tent`, `Rotten Egg`, `Egg`, `Sugar`, `Ladybug`, `Pyramids`, `Stonehenge`, `Mosquito Bites`, `Lipstick`, `Petra`, `Colosseum`, `Blush`, `Skunk`, `Fragrance`, `Marshmallow`, `Skiing`, `Foundation`). Top HUD shows `38 MOVES`, `Level 3 / 0/10`, `400 +`, `00000 +1` streak; bottom dock shows `Gear` circle + bright `Link` squircle + locked `Lightbulb` & `Compass` squircles. |
| `11.5s – 55.2s` | **Active Merging & Errors (`sheet_merge_13_19.jpg`, `sheet_butter_flour_60fps_*.jpg`, `sec_061.png`)** | Drag-and-drop moves `38 -> 0`: valid merges (`Butter + Flour`, `Foundation + Blush`, `Petra + Pyramids`, `Colosseum + Stonehenge`) turn spheres **persistent purple with bright pink-lavender rims** (`1.18x` radius); 3-word stack (`Rotten Egg + Gym Socks + Garbage` at `t ~ 55s`) turns **luminous emerald green with neon-mint rim and rising micro-bubbles**; invalid merges (`Colosseum`, `Butter`, `Skincare`, `Lipstick`, `Ladybug/Fragrance`, `Egg`, etc.) flash **both bubbles crimson red** (~200ms hold + ~600ms fade), rebound, consume `1` move, and reset streak. |
| `55.3s – 58.0s` | **`Out of Moves!` (`key_level_failed_1220.png`)** | Triggered at `0` moves when no pending clear remains. Displays hero green `+` double-arrows card `"Get Extra Moves"` and dual side-by-side pills (`+5 moves Free` / `+15 moves 1500` coins). |
| `58.0s – 59.5s` | **`Are you sure?`** | Clicking `X` opens `"Are you sure?"` with plump red crossed heart `"You will lose 1 Life!"`. |
| `59.5s – 66.5s` | **`Level 3 / Level failed!` & `Retry`** | Shows `"Level 3"` header, red crossed heart, `"Level failed!"`, wide green `Retry` button. |
| `66.5s – 72.0s` | **Retry Transition** | Smooth fade-to-black -> `Subcategories` showcase -> fresh Level 3 board drop (`38 MOVES`). |

## 3. UI Element Visual & Coordinate Proportions (`1220 × 2712`)

- **Top HUD (`y ≈ 0.045 – 0.145` normalized):** Royal violet `#5B42D8` capsules with subtle lighter top edge highlight (`~2px`), `MOVES` pill (`~19%` width) left, stacked double-capsule `Level N` / `0/10` (`~34%` width) center, `Coins` + `Streak +1` (`~25%` width) right.
- **Playable Area (`y ≈ 0.15 – 0.88`):** Single-word bubbles span `~19%` viewport width (`~5.2` bubbles per staggered row); 2-word stacks grow to `~22.5%` width; 3-word stacks reach `~24.5%` width.
- **Bottom Dock (`y ≈ 0.89 – 0.99`):** Full-width rounded royal violet bar (`#5F44E0`) housing circular `Gear` (`#EFEAFF` with `#5439B8` icon) + 3 squircle tiles (`Link`, `Lightbulb`, `Compass`, `radius ~16–18px` at 540w) with circular top-right status badges.
