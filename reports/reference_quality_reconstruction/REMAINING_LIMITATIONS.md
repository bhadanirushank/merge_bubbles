# Remaining Limitations & Honest Blockers

1. **Physical Android Device Testing Blocked (`ADB` Device Offline):**
   - Verified via `C:\Android\platform-tools\adb.exe devices -l`: `List of devices attached` is currently empty (no Android device connected or USB debugging offline during this session).
   - Verified `%APPDATA%\Godot\export_templates` contains no installed Android export templates (`4.7.2.stable`), and generating release APKs/AABs is also outside project scope.
   - Cross-device portrait layout fidelity across mobile resolutions (`360x640`, `390x844`, `540x960`, `540x1200`, `720x960`, `860x1920`, `1080x2400`, `1220x2712`) is verified instead via headless Godot `SubViewport` tests (`test_ui_layout.gd`, `8/8` passing) and OpenGL 3.3 Movie Maker gameplay captures (`after_level1.mp4`, `after_level2.mp4`, `after_level3.mp4`).
2. **Aspect-Ratio Differences (`9:16` vs `9:20` Tall Reference):**
   - Reference `VID_20261207_162939.mp4` (`860x1920`, aspect `0.448`) is slightly taller vertically than Godot's base viewport (`540x960`, aspect `0.5625`), giving slightly less vertical open cosmos height above settled bubble piles in `540x960` Movie Maker frames while keeping identical normalized horizontal proportions. Responsive scaling (`canvas_items`, `expand`) adapts dynamically on tall screens (`860x1920`, `1080x2400`, `1220x2712`).
3. **Artistic Variation:**
   - Custom nebula clouds (`bg_nebula_clouds.png`), open-licensed `Fredoka.ttf` (`OFL-1.1`), and bespoke GLSL shaders (`glass_bubble.gdshader`, `starfield_bg.gdshader`) are original / permissively licensed works matching the aesthetic quality and proportions of the reference without redistributing any proprietary APK textures, shaders, or fonts.
