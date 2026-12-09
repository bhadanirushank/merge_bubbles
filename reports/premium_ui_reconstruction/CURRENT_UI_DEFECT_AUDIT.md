# Current UI Defect Audit

Captured baseline screenshots in `reports/premium_ui_reconstruction/before_frames/` (`540x960` GTX 1650 OpenGL 3.3) revealed these critical presentation defects:

1. **Splash & Loading (`before_loading.png`):**
   - Lacks the publisher splash intro transition cleanly preceding loading.
   - `"MERGE BUBBLES"` uses a thin single-color label instead of a chunky glossy two-line 3D logo.
   - Mascot is a small flat 2D shape inside an opaque gradient ball rather than a sleeping 3D mascot inside an iridescent crescent moon.
   - Progress bar uses a flat green `ColorRect` instead of a glowing cyan-blue gradient pill, and ambient bubbles are thin outline rings.
2. **Home Screen (`before_home.png`):**
   - Top bar wraps Heart/Coin counters inside dark oblong pill buttons (`HeartsPillButton` / `CoinsPillButton`) with tiny `20x20` icons instead of overlapping dimensional Hero Icon + Lavender Value Pill + Green `+` badge; lacks the miniature locked avatar preview card top-left.
   - Extraneous `DailySpinButton` sits directly below settings instead of maintaining clean spacious parity (move/expose cleanly via the top-left Feature/Events card or dedicated icon badge without cluttering the spacious hero stage).
   - Center hero draws a flat geometric ring (`Panel`) behind an opaque flat 2D `mascot_home.png` ball; bubble is opaque and does not let cosmic stars shine through.
   - Bottom `PlayLevelButton` stretches nearly full width (`~60%+`) while `Gallery` and `Rank` sit inside dark purple rounded boxes rather than sculpted standalone icon+pill compositions.
3. **Modals (`before_in_game_settings.png`, `before_quit_confirm.png`, `before_level_failed.png`):**
   - Modals lack top-highlight / bottom-depth material gradients (`Panel` uses flat `#5741D9` fill).
   - Settings modal shows small low-contrast icons with `"Music: ON"` text captions inside the tray and stretches `"THEMES"` + `"Quit Level"` to identical widths (`220px`), whereas reference uses large circular icon toggles, a compact pill `"THEMES"` with brush icon, and a wider dimensional coral-red `"Quit Level"`.
   - Quit Confirm (`before_quit_confirm.png`) stacks `"Quit"` + `"Keep Playing"` without the recessed heart-X tray and `"Quit Level?"` heading.
   - Heart-X illustration (`icon_heart_x.png`) is flat 2D vector art lacking 3D shading, specular highlight, and recessed shadow.
4. **Theme Selection (`before_themes.png`):**
   - Confined inside a tiny `320x320` modal box over the home mascot instead of a full-screen darkened 3-column tall portrait card gallery with theme preview textures and crisp white active selection ring.
5. **Modal Capture Timing Bug (fixed in harness):**
   - `animate_modal_in` runs for `0.22s`; awaiting fixed frame counts at uncapped FPS snapped modals mid-fade (`alpha ~ 0.15`), now fixed via real elapsed timer waits in `capture_ui_screens.gd`.
