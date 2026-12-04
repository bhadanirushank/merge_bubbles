# Final Comparison — Audio & Drag-and-Drop Refinement

| Dimension | Before Refinement | After Refinement | Benchmark (`Screenrecorder-2026-12-03-17-40-41-614.mp4`) |
|---|---|---|---|
| **Audio Asset Coverage** | 12 sparse streams, raw tones | **25 calibrated 44.1 kHz PCM WAV streams** (`ambient_cosmos` 16s seamless loop + 24 event SFX) | Continuous calm space pad + glassy/chime transients |
| **Voice Management & Debounce** | Single `_sfx_player` & `_ui_player` (dropped overlapping SFX) | Pooled **10 `SFX` + 4 `UI` voices**, per-key cooldowns (`35–350ms`), priority eviction, app-pause handling | Clean polyphony with zero harsh clicks or cutoffs |
| **Mix Loudness & Range** | Unbalanced (`-11.3 LUFS` spikes vs quiet clips) | **`-23.2 LUFS`, `LRA 2.8 LU`** mixed OpenGL output | **`-21.1 LUFS`, `LRA 2.9 LU`** (`ref_audio.wav`) |
| **Duplicate UI Click Guard** | All buttons double-played `"click"` even on custom actions | `ui_sound_override` / `suppress_default_click` metadata (`PlayLevelButton`, toggles, Retry, locked controls) | Single clean audio response per interaction |
| **Invalid Drop Return Behavior** | Random knockback impulse (`INVALID_REBOUND_IMPULSE`); neighbors collapsed into vacated space | Immutable `DragSession` snapshot + reserved origin slot + **`0.18s` cubic ease-out glide back to exact origin** (`0.0000 px` land err, `0.9057 px` max settle across 55 tests) | `~167ms` linear/cubic return straight into preserved `(row 2, col 2)` slot (`sheet_skincare_25_28.jpg`) |
| **Error Highlight Timing** | Instant rebound displaced pile while flashing | `0.16s` crimson hold + `0.58s` smooth fade (`0.74s` total), neighbors completely undisturbed | `~0.73s` total crimson flash clearing cleanly |
| **Edge-Case & Touch Safety** | No formal drag state machine or mid-drag cancel recovery | Strictly validated `DragSession` state machine, empty/bounds/locked 0-move returns, multitouch extra-finger guard, pause cancel | Smooth responsive mobile touch feel |

## Inspection Artifacts Produced
- [after_gameplay.mp4](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/audio_drag_refinement/after_gameplay.mp4)
- [after_invalid_return_sheet.jpg](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/audio_drag_refinement/after_invalid_return_sheet.jpg)
- [after_overview_sheet.jpg](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/audio_drag_refinement/after_overview_sheet.jpg)
- [sheet_skincare_25_28.jpg](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/audio_drag_refinement/frames_25_29/sheet_skincare_25_28.jpg)
