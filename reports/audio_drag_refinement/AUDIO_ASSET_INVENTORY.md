# Audio Asset Inventory (`cohere/assets/audio/`)

All 25 original assets synthesized via `gen_audio.mjs` as 44.1 kHz 16-bit mono PCM `.wav` files, imported in Godot 4.7.2, and measured directly from disk.

| Filename | Key | Bus | Duration | Peak (dBFS) | RMS (dBFS) | Cooldown (ms) | Notes |
|---|---|---|---:|---:|---:|---:|---|
| `ambient_cosmos.wav` | `music` | `Music` | `16.00s` | `-11.7` | `-22.3` | — | 4-chord warm space pad; `s0=1140`, `sLast=837`, `LOOP_FORWARD` |
| `booster_activate.wav` | `booster` | `SFX` | `0.36s` | `-5.7` | `-14.2` | `35` | Booster chime sweep |
| `booster_unlock.wav` | `booster_unlock` | `SFX` | `0.52s` | `-4.7` | `-16.4` | `35` | Rising reward arpeggio |
| `bubble_deselect.wav` | `deselect` | `SFX` | `0.12s` | `-9.4` | `-20.7` | `60` | Soft release on cancel/empty drop |
| `bubble_grab.wav` | `grab` | `SFX` | `0.05s` | `-7.5` | `-15.4` | `45` | Tactile pickup glass pluck |
| `bubble_hover.wav` | `hover` | `SFX` | `0.03s` | `-11.1` | `-22.8` | `95` | Subtle hover proximity tick |
| `bubble_merge.wav` | `merge` | `SFX` | `0.24s` | `-5.0` | `-20.7` | `35` | Glassy upward pop (scaled across 8 streak steps) |
| `bubble_partial_green.wav` | `partial_green` | `SFX` | `0.30s` | `-4.7` | `-17.3` | `35` | Emerald stack near-completion glow chime |
| `category_pop.wav` | `pop` | `SFX` | `0.44s` | `-4.2` | `-17.4` | `35` | Resonant completed category pop |
| `coin_clink.wav` | `coin` | `SFX` | `0.14s` | `-6.4` | `-19.9` | `55` | Coin counter chime |
| `level_fail.wav` | `fail` | `SFX` | `0.54s` | `-5.7` | `-15.6` | `35` | Gentle downward triad |
| `level_win.wav` | `win` | `SFX` | `0.92s` | `-4.2` | `-16.8` | `35` | Warm major win fanfare |
| `low_moves.wav` | `low_moves` | `SFX` | `0.24s` | `-8.4` | `-19.0` | `350` | Subtle warning pulse (`moves <= 5`) |
| `merge_error.wav` | `error` | `SFX` | `0.21s` | `-5.7` | `-16.6` | `80` | Low warm muted thud/boop (contrast vs merge) |
| `play_start.wav` | `play_start` | `UI` | `0.22s` | `-6.4` | `-16.9` | `35` | Bright upward start swell |
| `popup_close.wav` | `popup_close` | `UI` | `0.09s` | `-10.5` | `-20.7` | `70` | Gentle descending whoosh |
| `popup_open.wav` | `popup_open` | `UI` | `0.11s` | `-9.9` | `-20.3` | `70` | Gentle ascending whoosh |
| `revive.wav` | `revive` | `SFX` | `0.38s` | `-5.0` | `-16.2` | `35` | Extra moves lift chime |
| `streak_bonus.wav` | `streak` | `SFX` | `0.34s` | `-5.0` | `-16.0` | `35` | +1 move streak sparkle |
| `subcat_transform.wav` | `subcat_transform` | `SFX` | `0.36s` | `-5.4` | `-17.1` | `35` | Subcategory morph harmonic |
| `toggle_off.wav` | `toggle_off` | `UI` | `0.06s` | `-9.4` | `-19.6` | `35` | Falling micro click |
| `toggle_on.wav` | `toggle_on` | `UI` | `0.06s` | `-9.4` | `-19.4` | `35` | Rising micro click |
| `ui_click.wav` | `click` | `UI` | `0.04s` | `-9.4` | `-20.1` | `45` | Soft glass button tap |
| `ui_disabled.wav` | `ui_disabled` | `UI` / `SFX` | `0.08s` | `-8.9` | `-19.3` | `90` | Low dull disabled thump |
| `wave_drop.wav` | `wave` | `SFX` | `0.32s` | `-7.5` | `-17.9` | `35` | Cascading wave chime |
