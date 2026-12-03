# 06 — UI Style Guide & Art Direction (`Cohere`)

## 1. Visual Identity & Proportions (Derived from `1220×2712` Android Evidence)

- **Reference Aspect:** `540×960` base logical viewport with `canvas_items` + `expand` stretch, verified across `540×1200` (20:9 modern phone), `540×960` (16:9), and `720×960` (3:4 tablet).
- **Theme:** Deep Cosmic Starfield & Iridescent Glass ("Space" default theme + unlockable gradient/starry themes).

## 2. Locked Color Palette

| Role | Hex | Usage |
|---|---|---|
| **Deep Space Top** | `#071124` | Night-sky background top gradient |
| **Cosmic Navy Mid** | `#0C1E3C` | Background mid-nebula |
| **Nebula Teal Glow** | `#133457` | Subtle lower/diagonal Milky Way glow |
| **Primary Violet Pill** | `#5741D9` | HUD capsules (`MOVES`, `Level N`, `Streak`), modals, bottom dock |
| **Deep Violet Inset** | `#3B299C` | Recessed modal trays, empty streak pips, locked booster wells |
| **Soft Lavender** | `#C8C2FA` | Secondary buttons (`THEMES`, circular icon fills, `X` close button) |
| **Action Green** | `#2CC95A` -> `#1FA548` | `Level N` Play button, `Claim`, `Retry`, `Refill`, progress fills |
| **Warning / Quit Coral** | `#E65345` | `Quit Level` button, Heart-X icon, invalid-merge flash |
| **Gold Coin / Ad Accent** | `#FFC933` | Coin badges, `+5 moves Free` button, Lightbulb/Link booster highlights |
| **Cyan Category Orb** | `#39B5E8` -> `#1E6FD9` | Completed category bubble & sparkle state |
| **Emerald 3-Stack** | `#39A874` -> `#247A58` | Near-complete (`size - 1`) bubble stack |
| **Magenta-Pink 2-Stack Rim** | `#E892F5` | 2-word partial stack rim highlight |
| **Text Primary** | `#FFFFFF` with `#18134A` `outline_size = 5–7` | Bubble labels, HUD numerals, modal headers |

## 3. Layout Zones (Percentage of Safe Viewport Height)

- **Top Safe Margin:** `OS.has_feature("mobile")` dynamic safe-area inset (`~36px` at 540w).
- **HUD Row (`~0% – 13%`):**
  - Top-left (`18%` width): `MOVES` rounded pill (`#5741D9`, green double-arrow icon + large bold numeral + `MOVES` sublabel).
  - Top-center (`34%` width): Two-tier cloud pill (`Level N` top tab, `X/Y` green progress bar lower pill).
  - Top-right (`28%` width): Stacked coin pill (`Coin + 1550 + '+'`) above 5-pip Streak `+1` pill.
- **Tutorial Banner (`~16% – 27%` when active):** Centered rounded violet card (`#5741D9`, `corner_radius = 28`) with highlighted key phrase in `#F08DF5`.
- **Playable Physics Heap (`~14% – 87%`):** Full width minus `12px` side padding; floor boundary sits cleanly at `dock_top_y - 4px` so bubbles rest right above the dock without clipping behind it.
- **Bottom Dock (`87% – 100%`):** Rounded-top (`corner_radius_top = 34`) violet bar (`#5741D9`) holding:
  1. **Settings Gear** (far left)
  2. **Link** (center-left, padlock or charge badge)
  3. **Lightbulb** (center-right, padlock or charge badge)
  4. **Compass** (far right, padlock or charge badge)

## 4. Typography & Readability

- Clean rounded bold sans-serif (bundled original open-licensed font or Godot crisp fallback with `outline_size` + `shadow_offset = (0, 2)`).
- **Dynamic Bubble Word Sizing:** Font size automatically adapts based on longest word character count (`18px` for short single words, scaling smoothly down to `12px` for long words like `"Mediterranean"` or 3-line stacks) so text never clips outside the bubble circle.
