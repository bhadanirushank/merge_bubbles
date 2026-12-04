# Audio Event Mapping — Merge Bubbles (`cohere`)

All 25 audio keys registered in `cohere/scripts/services/audio_manager.gd` map to dedicated game events with cooldown debouncing and priority voice stealing (`10` SFX pool + `4` UI pool + `1` seamless Music player).

| Event | Trigger Location | AudioManager Call | Stream Key | Grounding Status |
|---|---|---|---|---|
| Background Music Loop | `AudioManager._ready()` / `start_music()` | `start_music()` | `music` (`ambient_cosmos.wav`) | Observed continuous loop (`0–72s`) |
| App Background Pause/Resume | `AudioManager._notification()` | `stream_paused` toggle | `music` | Matches mobile background etiquette |
| Play / Retry Button | `home_view.gd` / `modals.gd` (`FailedRetryButton`) | `play_ui("play_start")` | `play_start` | Observed gameplay transition |
| Standard Button Tap | `ui_theme.gd` (`attach_press_bounce`) | `play_ui("click")` | `click` | Clean tactile UI feedback (original polish) |
| Locked / Disabled Action | `ui_theme.gd`, `main.gd`, `modals.gd`, `board_controller.gd` | `play_ui/play_sfx("ui_disabled")` | `ui_disabled` | Subtle muted tap for locked states |
| Modal Open / Close | `modals.gd` (`_push_card`, `close_top`) | `play_ui("popup_open" / "popup_close")` | `popup_open`, `popup_close` | Soft whoosh transitions (original polish) |
| Music / SFX / Haptics Toggle | `modals.gd` (`_make_toggle_row`) | `play_ui("toggle_on" / "toggle_off")` | `toggle_on`, `toggle_off` | Bidirectional switch feedback |
| Bubble Pickup | `board_controller.gd` (`_begin_pointer`) | `play_sfx("grab")` | `grab` | Observed high transient (`~26.22–26.38s`) |
| Merge Target Hover | `board_controller.gd` (`_update_hover_target`) | `play_sfx("hover")` | `hover` | Debounced `95ms` subtle glass tick |
| Empty / Bounds Cancel Drop | `board_controller.gd` (`_end_pointer`) | `play_sfx("deselect")` | `deselect` | Soft release tick (0 moves spent) |
| Valid Merge + Streak Scale | `board_controller.gd` (`_commit_valid_merge`) | `play_merge_streak(step)` | `merge` | Observed bright merge transient (`17.24s`, `27.12s`) |
| Near-Complete Emerald Stack | `board_controller.gd` (`_commit_valid_merge`) | `play_sfx("partial_green")` | `partial_green` | Rich 2-tone shimmer before pop |
| Invalid Merge Rejection | `board_controller.gd` (`_resolve_drop`) | `play_sfx("error")` | `error` | Observed low muted boop (`~26.65s`) |
| Completed Category Pop | `board_controller.gd` (`_pop_single_category`) | `play_sfx("pop")` | `pop` | Resonant glass pop shimmer |
| Subcategory Transform | `board_controller.gd` (`_pop_single_category`) | `play_sfx("subcat_transform")` | `subcat_transform` | Harmonic morph shimmer |
| New Wave Drop | `board_controller.gd` (`_spawn_wave`) | `play_sfx("wave")` | `wave` | Gentle cascading bell texture |
| Streak Bonus / Coin Gain | `board_controller.gd`, `particle_manager.gd`, `main.gd` | `play_sfx("streak" / "coin")` | `streak`, `coin` | Crisp reward feedback |
| Low Moves Warning (<= 5) | `board_controller.gd` (`_check_low_moves_audio`) | `play_sfx("low_moves")` | `low_moves` | Triggers once when dropping `<= 5` moves |
| Booster Use / Unlock | `board_controller.gd`, `main.gd` | `play_sfx("booster" / "booster_unlock")` | `booster`, `booster_unlock` | Distinct sparkle / fanfare |
| Revive / Win / Fail | `board_controller.gd`, `main.gd` | `play_sfx("revive" / "win" / "fail")` | `revive`, `win`, `fail` | Outcome stingers |

## Duplicate-Trigger & Debounce Safeguards
- Buttons with custom sound (`PlayLevelButton`, `FailedRetryButton`, settings toggles, locked themes) set `ui_sound_override` or `suppress_default_click` metadata so `UITheme.attach_press_bounce()` never double-fires `"click"`.
- Per-key cooldowns (`COOLDOWN_MS`: e.g., `hover: 95ms`, `error: 80ms`, `click: 45ms`, `low_moves: 350ms`) prevent burst stacking.
