# Ocean Kingdom Visual Direction (`VISUAL_DIRECTION.md`)

## Creative & Aesthetic Identity
- **Genre Positioning:** Stylized underwater fantasy word-merge puzzle (*Merge Bubbles — Ocean Kingdom*).
- **Core Mood:** Luminous shallow-to-abyssal ocean depth, calm tranquil center clarity, tactile pearl-glass surfaces, warm seashell gold rewards, and coral-pink accents.
- **Unrelated Prior Identity Removed:** Replaced all cosmic/space dominant indigo & royal-violet fills (`#6946F6`, `#5630DC`, `#4521C2`), astronaut moon imagery, and cosmic nebula starfields with unified Deep Ocean / Ocean Teal / Aqua Glass surfaces.

## Locked Color Tokens (`cohere/scripts/ui/ui_theme.gd`)
| Token | Hex | Semantic Role |
|---|---|---|
| `COL_DEEP_OCEAN` | `#062D46` | Primary abyssal depth backdrop & dark contrast text on light pills |
| `COL_OCEAN_TEAL` | `#087F96` | OceanModal base body gradient, secondary HUD icon ink, locked cards |
| `COL_AQUA_GLASS` | `#42D9D0` | Luminous aqua borders, selected highlights, caustic gleams, progress bar |
| `COL_PEARL_GOLD` | `#FFE0A3` | Outer halo frame on primary hero CTAs, reward/tutorial headlines, gold coins |
| `COL_CORAL_PINK` | `#FF8D91` | Coral heart cues, octopus cheek/suction-cup accents, low-move warnings |
| `COL_PEARL_WHITE` | `#E9FFF8` | High-contrast body/label text & circular pearl-white utility buttons |

## Typography & Hierarchy
- Primary UI typeface: Bold rounded `Fredoka` (`700` weight via `UITheme.get_rounded_font`), with system/CJK fallback stack covering all 9 localized scripts (`en, tr, es, ja, de, fr, pt, ru, ko`).
- Outline & shadow discipline: Deep-ocean shadow (`Color(0.015, 0.10, 0.18, 0.64)`) and dark-ocean bubble outline (`Color(0.02, 0.14, 0.22, 0.92)`) guarantee readable white word text over shimmering sunlit water backgrounds.

## Original Brand Packaging
- `cohere/assets/textures/logo_merge_bubbles.png`: Original extruded glossy aqua-pearl `"MERGE BUBBLES"` title over an arched teal-and-gold `"OCEAN KINGDOM"` banner.
- Bundle ID (`com.cohere.mergebubbles`) and `"cohere"` publisher splash mark preserved intact.
