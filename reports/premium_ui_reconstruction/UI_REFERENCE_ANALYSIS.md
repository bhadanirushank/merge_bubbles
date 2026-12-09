# UI Reference Analysis

**Primary Benchmark:** `C:\Users\rushank\Videos\Screen Recordings\Screen Recording 2026-12-08 191145.mp4` (`408x910`, `30 FPS`, `50.70s`, `1521` frames).

## Scene Breakdown & Key Measurements (Normalized to `W x H`)

| Scene | Timestamp | Key Composition |
| :--- | :--- | :--- |
| Publisher Splash | `00:01–00:05` | Saturated indigo-violet vertical/radial gradient (`#5863FF` -> `#474EE8`), crisp white centered rounded wordmark (`~10% H` height), smooth crossfade into loading. |
| Consent / Permissions | `~00:06`, `~00:25` | Native OS dialogs in recording. Preserved via real Godot/platform APIs without fake system popups or copied third-party legal text. |
| Loading Screen | `00:07–00:26` | Deep starry cosmos background, upper chunky 2-line logo (`y: 0.12–0.30`), luminous translucent crescent moon cradling sleeping cyan mascot (`y: 0.33–0.61`), dark translucent quote box (`y: 0.64–0.73`), cyan-blue gradient progress bar (`w: 0.72 W`, `y: 0.77`), playful `Bubbling..` label (`y: 0.83`), slow floating small glass bubbles. |
| In-Game Settings | `00:35–00:37` | Centered purple modal card (`w: 0.86 W`, `y: 0.27–0.70`), upper-right circular close `X`, `"Settings"` title, recessed inner tray (`y: 0.35–0.50`) holding 3 large circular lavender-white buttons (Music, Sound, Haptics), compact pill `"THEMES"` (`w: 0.38 W`, `y: 0.525`), wide red `"Quit Level"` (`w: 0.62 W`, `y: 0.605`). |
| Quit Confirmation | `00:39–00:41` | Modal card (`w: 0.86 W`, `y: 0.23–0.74`), title `"Quit Level?"`, large recessed inner tray (`y: 0.31–0.63`) with dimensional coral-red heart + dark-red inset `X` + bold white `"You will lose 1 Life!"`, wide red `"Quit"` button (`y: 0.655`). |
| Level Failed | `00:41–00:43` | Modal card (`w: 0.86 W`, `y: 0.26–0.72`), dynamic title `"Level N"`, recessed tray with large coral-red heart-X + `"Level failed!"`, wide luminous green `"Retry"` button with soft lavender rim (`y: 0.615`). |
| Home Screen | `00:43–00:44.5`, `00:47–00:50.7` | Top bar (`y: 0.05–0.13`): left locked feature card (`w: 0.16 W`) with `"Lvl 21"` pill; center-left red 3D heart + heart count over lavender `"MM:SS"` timer pill + green `+` badge; center-right 3D gold coin + lavender coin pill + green `+` badge; top-right circular lavender settings button. Center hero (`y: 0.28–0.64`): 3D cyan space mascot in transparent spherical helmet seated on large transparent cyan-pink iridescent glass bubble + 3 orbiting small glass bubbles. Bottom deck (`y: 0.78–0.88`): sculpted Gallery notebook (left), prominent framed green `"Level N"` button (`w: 0.48 W`, center), sculpted Leaderboard trophy with `"Lvl 21"` lock pill (right). |
| Theme Selection | `00:44.5–00:47` | Darkened full-screen cosmic backdrop (`alpha ~ 0.86`), centered `"Theme"` title + top-right close `X`, scrollable 3-column tall portrait card grid (`aspect ~ 1:1.58`, narrow `10px` gutters), preview sky art on unlocked cards, purple surface + `"Complete N levels"` on locked cards, dark-purple bottom label strip, crisp white border on active theme. |
| Locked Feedback | `00:47–00:50.7` | Centered bold white overlay text `"Reach level 21 to unlock Leaderboard"` with soft indigo shadow directly over screen center (`~2.0s` fade in/hold/fade out). |
