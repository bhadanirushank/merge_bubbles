# UI Animation Specification

| Animation | Timing & Easing | Notes |
| :--- | :--- | :--- |
| **Publisher Splash -> Loading** | `0.28 * dur` hold (`0.95->1.0` scale), `0.14 * dur` crossfade | Seamless fade into cosmic loading layer without restarting starfield |
| **Loading Moon Float & Breathe** | `sin(t * 1.9) * 6.0 px`, scale `1.0 ± 0.015` at `1.4 rad/s` | Slow calm cosmic float; 4 independent live glass bubbles drift at `1.15 rad/s` |
| **Home Hero Idle** | Big glass bubble `sin(t * 1.45) * 4.5 px`; Mascot `sin(t * 1.85 + 0.45) * 6.0 px` + `1.0 ± 0.014` breath | Asynchronous phases prevent stiff locked bobbing |
| **Button Press Bounce** | Press: `0.95x` in `0.06s` (`TRANS_QUAD EASE_OUT`); Release: `1.0x` in `0.12s` (`TRANS_BACK EASE_OUT`) | Wired once per button via `UITheme.attach_press_bounce`; audio cooldown preserved |
| **Modal Enter / Exit** | In: `0.22s` (`0.86->1.0`, `TRANS_BACK EASE_OUT`, `0.16s` dim); Out: `0.15s` (`1.0->0.90`, `TRANS_QUAD EASE_IN`) | Blocks background input immediately (`MOUSE_FILTER_STOP`) |
| **Locked Leaderboard Notice** | `0.16s` fade in -> `1.6s` hold -> `0.28s` fade out | Cleared cleanly when pushing full modals via `_clear_notices()` |
