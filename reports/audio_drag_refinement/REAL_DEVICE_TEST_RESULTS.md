# Real Device & Desktop OpenGL Runtime Test Results

## 1. Physical Android Device Check (`adb`)
- Executed `"C:\Android\platform-tools\adb.exe" devices -l`
- Output: `List of devices attached` (no physical Android USB/Wi-Fi device connected in this session).
- **Honest Status:** Live APK deployment and on-device touch latency testing on physical Android hardware were **not executed** due to zero attached ADB devices. Responsive mobile viewport bounds were verified across 4 portrait viewport presets in `tests/test_ui_layout.gd` (`FAILED=0`).

## 2. Desktop GPU OpenGL 3.3 Movie Maker Runtime Verification
- Executed real-rendered OpenGL 3.3 Compatibility capture (`NVIDIA GeForce GTX 1650`) at `540x960 @ 60 FPS`:
  - Output artifact: `reports/audio_drag_refinement/after_gameplay.mp4` (`582` frames, `9.70s`)
  - Recorded CPU frame time: `1.38 ms/frame` avg; GPU frame time: `1.23 ms/frame` avg.
  - Observed invalid drag-and-drop trace in runtime capture:
    - `MOVIE_INVALID_START origin=(63.66703, 804.3575) target=(424.7484, 804.7634)`
    - `MOVIE_INVALID_END landed=(63.28046, 804.5189)` (`0.42 px` net delta across a `361.1 px` horizontal cross-board drag, `MOVES 35 -> 34`, crimson flash hold/fade verified visually in `after_invalid_return_sheet.jpg`).
  - Extracted mixed audio track (`after_audio.wav`, `ebur128`): **`I: -23.2 LUFS`**, **`LRA: 2.8 LU`**, closely matching the reference mix (`I: -21.1 LUFS`, `LRA: 2.9 LU`).
