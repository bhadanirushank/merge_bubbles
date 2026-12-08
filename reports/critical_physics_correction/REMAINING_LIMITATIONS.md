# Remaining Limitations

1. **Physical Android Hardware Validation:**
   - `C:\Android\platform-tools\adb.exe devices -l` returned `List of devices attached` (no physical Android device connected over ADB during this session), and `%APPDATA%\Godot\export_templates` has no `4.7.2.stable` Android export templates installed.
   - Real-device touch latency, Android GPU thermal throttling, and physical screen refresh timing (90/120 Hz on mobile hardware) remain unverified on hardware; physics kinematics and responsive UI scaling across `360x640`, `390x844`, `540x960`, `540x1200`, `720x960`, `860x1920`, `1080x2400`, and `1220x2712` are verified via headless Godot `SubViewport` suites, 50 seeded stress scenarios, and Windows OpenGL 3.3 Movie Maker renders (`after_level1.mp4`, `after_level2.mp4`).
2. **Pre-Rendered Video Captures Excluded from Git:**
   - Full `.mp4` gameplay videos and raw extracted `ref_frames/`, `def_frames/`, and `after_frames/` dumps are stored locally under `reports/critical_physics_correction/` and excluded from version control via `.gitignore` while comparison plate `compare_defects_before_after.png` and all 11 reports are committed.
