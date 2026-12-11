# Baby Octopus Mascot & Animation System (`MASCOT_SYSTEM.md`)

## Character Identity
Replaced the previous space-helmet mascot completely with an original stylized 3D **Baby Octopus** character family across all screens:
- **Silhouette & Proportions:** Chubby rounded head, eight softly curled short tentacles, large glossy sapphire-teal expressive eyes, soft aqua-turquoise skin (`#42D9D0`–`#26B8C9`) with delicate coral-pink (`#FF8D91`) cheek blush and tentacle undersides.
- **Original Assets (`cohere/assets/textures/`):**
  - `mascot_home.png` (`512x512` RGBA): Welcoming smiling idle octopus with raised waving tentacle, matted cleanly onto transparent alpha via `reports/ocean_kingdom_transformation/matte_ocean_assets.ps1`.
  - `mascot_splash.png` (`512x512` RGBA): Peaceful sleeping baby octopus curled inside an iridescent giant ocean pearl resting on a seashell cradle for Loading.
  - `mascot_win.png` (`512x512` RGBA): Joyful crowned baby octopus raising two tentacles to hold up a luminous golden pearl for Victory (`PERFECT!`).
  - `mascot_sad.png` (`512x512` RGBA): Endearing mildly-disappointed encouraging baby octopus shown alongside the Coral Heart-X (`icon_heart_x.png`) on the Level Failed popup.
  - `icon_home_feature_card.png` (`256x256` RGBA): Deep-ocean gold-rimmed cameo badge framing the baby octopus for the top-left Home Explorer Hub shortcut.

## Animation States Implemented
- **Home Idle & Buoyancy (`cohere/scripts/ui/home_view.gd`):** Continuous delta-driven vertical buoyancy wave, delicate gentle rotation tilt (`sin(_bob_time * 1.15) * 0.036`), subtle organic squash/stretch breathing (`scale.x` / `scale.y` counter-phase oscillation), centered inside the glowing translucent water-pearl dome (`_big_bubble`, `248x248` px).
- **Interactive Tap Reaction:** Tapping the octopus (`MascotTapButton`) triggers `_mascot_react_t` playful elastic hop + squash-and-stretch wiggle accompanied by a water-pearl chime (`AudioManager.play_sfx("merge")`).
- **Splash Sleep Drift (`cohere/scripts/ui/splash_view.gd`):** Gentle vertical pearl float + subtle calm breathing expansion during loading progress.
- **Win Celebration & Retry Empathy (`cohere/scripts/ui/modals.gd`):** Contextual `mascot_win.png` celebration and `mascot_sad.png` gentle encouragement integrated inside the `OceanModal` animated pop-in cards.
